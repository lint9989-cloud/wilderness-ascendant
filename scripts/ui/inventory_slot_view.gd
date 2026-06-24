class_name InventorySlotView
extends PanelContainer

const ItemDisplayCatalogScript := preload("res://scripts/ui/item_display_catalog.gd")
const GameUiStyleFactoryScript := preload("res://scripts/ui/game_ui_style_factory.gd")

var _item_id: String = ""
var _swatch: ColorRect
var _name_label: Label
var _count_label: Label

func _ready() -> void:
	_build_interface()
	clear_slot()

## Displays one acquired item stack inside this fixed inventory slot.
func set_item(item_id: String, count: int) -> void:
	if item_id.is_empty() or count <= 0:
		clear_slot()
		return

	_item_id = item_id
	var item_color := ItemDisplayCatalogScript.get_item_color(item_id)
	add_theme_stylebox_override("panel", GameUiStyleFactoryScript.make_slot_style(item_color))
	_swatch.color = item_color
	_swatch.visible = true
	_name_label.text = ItemDisplayCatalogScript.get_display_name(item_id)
	_count_label.text = "×%d" % count
	tooltip_text = ItemDisplayCatalogScript.get_display_name(item_id)

## Clears item-specific visuals while preserving the slot frame and dimensions.
func clear_slot() -> void:
	_item_id = ""
	add_theme_stylebox_override("panel", _make_empty_slot_style())

	if _swatch != null:
		_swatch.visible = false

	if _name_label != null:
		_name_label.text = ""

	if _count_label != null:
		_count_label.text = ""

	tooltip_text = "空槽位"

## Returns the item currently displayed by this slot, or an empty string.
func get_item_id() -> String:
	return _item_id

## Returns true when this slot currently has no acquired item.
func is_empty() -> bool:
	return _item_id.is_empty()

func _build_interface() -> void:
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 7)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_right", 7)
	margin.add_theme_constant_override("margin_bottom", 6)
	add_child(margin)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 3)
	margin.add_child(layout)

	_swatch = ColorRect.new()
	_swatch.custom_minimum_size = Vector2(0.0, 5.0)
	_swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.add_child(_swatch)

	_name_label = Label.new()
	_name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_name_label.add_theme_font_size_override("font_size", 11)
	layout.add_child(_name_label)

	_count_label = Label.new()
	_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_count_label.add_theme_font_size_override("font_size", 14)
	layout.add_child(_count_label)

func _make_empty_slot_style() -> StyleBoxFlat:
	var style := GameUiStyleFactoryScript.make_slot_style(Color(0.30, 0.32, 0.31))
	style.bg_color = Color(0.03, 0.035, 0.033, 0.78)
	style.border_color = Color(0.30, 0.32, 0.31, 0.42)
	return style
