class_name InventoryCraftingHud
extends CanvasLayer

const GameUiStyleFactoryScript := preload("res://scripts/ui/game_ui_style_factory.gd")
const InventorySlotViewScript := preload("res://scripts/ui/inventory_slot_view.gd")

const INVENTORY_WIDTH: float = 500.0
const HOTBAR_SLOT_SIZE := Vector2(70.0, 60.0)
const INVENTORY_SLOT_SIZE := Vector2(106.0, 78.0)
const HOTBAR_SLOT_COUNT: int = 8
const INPUT_LOCK_ID: String = "inventory_menu"

@export var player_path: NodePath

var _player: GamePlayer
var _inventory_panel: PanelContainer
var _toggle_button: Button
var _inventory_slots: Array[InventorySlotViewScript] = []
var _hotbar_slots: Array[InventorySlotViewScript] = []
var _feedback_label: Label

func _ready() -> void:
	_player = get_node_or_null(player_path) as GamePlayer
	_build_interface()
	set_menu_open(false)
	_update_interface()

func _process(_delta: float) -> void:
	_update_interface()

func _input(event: InputEvent) -> void:
	var key_event := event as InputEventKey

	if key_event == null or not key_event.pressed or key_event.echo:
		return

	if key_event.keycode == KEY_TAB or key_event.keycode == KEY_I:
		set_menu_open(not is_menu_open())
		get_viewport().set_input_as_handled()
	elif key_event.keycode == KEY_ESCAPE and is_menu_open():
		set_menu_open(false)
		get_viewport().set_input_as_handled()

## Opens or closes the inventory drawer and updates its gameplay input lock.
func set_menu_open(is_open: bool) -> void:
	if _inventory_panel != null:
		_inventory_panel.visible = is_open

	if _toggle_button != null:
		_toggle_button.button_pressed = is_open

	if _player != null:
		_player.set_gameplay_input_lock(INPUT_LOCK_ID, is_open)

## Returns whether the inventory drawer is visible.
func is_menu_open() -> bool:
	return _inventory_panel != null and _inventory_panel.visible

## Refreshes fixed slot visuals from the player's current inventory data.
func refresh_slots() -> void:
	_update_slot_views()

func _build_interface() -> void:
	_build_hotbar()
	_build_toggle_button()
	_build_inventory_drawer()

func _build_hotbar() -> void:
	var hotbar := HBoxContainer.new()
	hotbar.name = "QuickBar"
	hotbar.anchor_left = 0.5
	hotbar.anchor_top = 1.0
	hotbar.anchor_right = 0.5
	hotbar.anchor_bottom = 1.0
	hotbar.offset_left = -300.0
	hotbar.offset_top = -78.0
	hotbar.offset_right = 300.0
	hotbar.offset_bottom = -18.0
	hotbar.alignment = BoxContainer.ALIGNMENT_CENTER
	hotbar.add_theme_constant_override("separation", 5)
	add_child(hotbar)

	for _slot_index in range(HOTBAR_SLOT_COUNT):
		var slot: InventorySlotViewScript = InventorySlotViewScript.new()
		slot.custom_minimum_size = HOTBAR_SLOT_SIZE
		hotbar.add_child(slot)
		_hotbar_slots.append(slot)

func _build_toggle_button() -> void:
	_toggle_button = Button.new()
	_toggle_button.name = "InventoryToggle"
	_toggle_button.text = "行囊"
	_toggle_button.toggle_mode = true
	_toggle_button.anchor_left = 1.0
	_toggle_button.anchor_top = 1.0
	_toggle_button.anchor_right = 1.0
	_toggle_button.anchor_bottom = 1.0
	_toggle_button.offset_left = -104.0
	_toggle_button.offset_top = -58.0
	_toggle_button.offset_right = -18.0
	_toggle_button.offset_bottom = -18.0
	_toggle_button.tooltip_text = "查看背包"
	GameUiStyleFactoryScript.style_button(_toggle_button, Color(0.56, 0.48, 0.28))
	_toggle_button.pressed.connect(_on_toggle_pressed)
	add_child(_toggle_button)

func _build_inventory_drawer() -> void:
	_inventory_panel = PanelContainer.new()
	_inventory_panel.name = "InventoryMenu"
	_inventory_panel.anchor_left = 1.0
	_inventory_panel.anchor_top = 0.0
	_inventory_panel.anchor_right = 1.0
	_inventory_panel.anchor_bottom = 1.0
	_inventory_panel.offset_left = -INVENTORY_WIDTH - 18.0
	_inventory_panel.offset_top = 96.0
	_inventory_panel.offset_right = -18.0
	_inventory_panel.offset_bottom = -92.0
	_inventory_panel.add_theme_stylebox_override("panel", GameUiStyleFactoryScript.make_panel_style())
	add_child(_inventory_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	_inventory_panel.add_child(margin)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	margin.add_child(layout)

	var header := HBoxContainer.new()
	layout.add_child(header)

	var title := Label.new()
	title.text = "行囊"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 18)
	header.add_child(title)

	var close_button := Button.new()
	close_button.text = "×"
	close_button.custom_minimum_size = Vector2(30.0, 30.0)
	close_button.tooltip_text = "关闭"
	GameUiStyleFactoryScript.style_button(close_button, Color(0.42, 0.31, 0.28))
	close_button.pressed.connect(set_menu_open.bind(false))
	header.add_child(close_button)

	var description := Label.new()
	description.text = "当前携带物品"
	description.add_theme_font_size_override("font_size", 12)
	description.add_theme_color_override("font_color", Color(0.72, 0.72, 0.67))
	layout.add_child(description)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	layout.add_child(scroll)

	var grid := GridContainer.new()
	grid.name = "InventoryGrid"
	grid.columns = 4
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(grid)

	for _slot_index in range(PlayerInventory.SLOT_CAPACITY):
		var slot: InventorySlotViewScript = InventorySlotViewScript.new()
		slot.custom_minimum_size = INVENTORY_SLOT_SIZE
		grid.add_child(slot)
		_inventory_slots.append(slot)

	_feedback_label = Label.new()
	_feedback_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_feedback_label.add_theme_font_size_override("font_size", 11)
	_feedback_label.add_theme_color_override("font_color", Color(0.72, 0.72, 0.67))
	layout.add_child(_feedback_label)

func _update_interface() -> void:
	if _player == null:
		return

	_update_slot_views()

	if not is_menu_open():
		return

	_feedback_label.text = _player.get_last_interaction_message()

func _update_slot_views() -> void:
	if _player == null:
		return

	var inventory := _player.get_inventory()

	for slot_index in range(_inventory_slots.size()):
		_update_slot(_inventory_slots[slot_index], inventory, slot_index)

	for slot_index in range(_hotbar_slots.size()):
		_update_slot(_hotbar_slots[slot_index], inventory, slot_index)

func _update_slot(slot: InventorySlotViewScript, inventory: PlayerInventory, slot_index: int) -> void:
	var item_id := inventory.get_slot_item_id(slot_index)

	if item_id.is_empty():
		slot.clear_slot()
	else:
		slot.set_item(item_id, inventory.get_slot_item_count(slot_index))

func _on_toggle_pressed() -> void:
	set_menu_open(_toggle_button.button_pressed)
