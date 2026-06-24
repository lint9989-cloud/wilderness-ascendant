class_name CraftingRecipeDetailPanel
extends PanelContainer

signal craft_requested(recipe_id: String)

const ItemDisplayCatalogScript := preload("res://scripts/ui/item_display_catalog.gd")
const GameUiStyleFactoryScript := preload("res://scripts/ui/game_ui_style_factory.gd")

var _player: GamePlayer
var _recipe_id: String = PlayerCraftingSystem.STONE_AXE
var _material_count_labels: Dictionary = {}
var _recipe_title: Label
var _description_label: Label
var _materials_container: VBoxContainer
var _owned_label: Label
var _status_label: Label
var _craft_button: Button

func _ready() -> void:
	_build_interface()
	set_recipe(_recipe_id)

## Assigns the player data source read by this recipe detail component.
func setup_player(player: GamePlayer) -> void:
	_player = player
	update_view()

## Replaces the displayed recipe and rebuilds its material rows.
func set_recipe(recipe_id: String) -> void:
	if recipe_id not in PlayerCraftingSystem.get_recipe_ids():
		return

	_recipe_id = recipe_id
	_rebuild_material_rows()
	update_view()

## Refreshes recipe name, material counts, availability, and button state.
func update_view() -> void:
	if _player == null or _recipe_title == null:
		return

	var inventory := _player.get_inventory()
	var requirements := PlayerCraftingSystem.get_recipe_requirements(_recipe_id)
	_recipe_title.text = ItemDisplayCatalogScript.get_display_name(_recipe_id)
	_description_label.text = ItemDisplayCatalogScript.get_recipe_description(_recipe_id)
	_owned_label.text = "持有 %d" % inventory.get_count(_recipe_id)

	for material_id in _material_count_labels.keys():
		var count_label := _material_count_labels[material_id] as Label
		var owned_count := inventory.get_count(material_id)
		var required_count := int(requirements.get(material_id, 0))
		count_label.text = "%d / %d" % [owned_count, required_count]
		count_label.add_theme_color_override(
			"font_color",
			Color(0.48, 0.82, 0.42) if owned_count >= required_count else Color(0.92, 0.38, 0.30)
		)

	var can_craft := _player.get_crafting_system().can_craft(inventory, _recipe_id)
	_craft_button.disabled = not can_craft
	_craft_button.text = "制作 %s" % ItemDisplayCatalogScript.get_display_name(_recipe_id)
	_status_label.text = "材料齐全" if can_craft else "材料不足"
	_status_label.add_theme_color_override(
		"font_color",
		Color(0.48, 0.82, 0.42) if can_craft else Color(0.92, 0.38, 0.30)
	)

func _build_interface() -> void:
	add_theme_stylebox_override("panel", GameUiStyleFactoryScript.make_panel_style())

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_bottom", 12)
	add_child(margin)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 7)
	margin.add_child(layout)

	_recipe_title = Label.new()
	_recipe_title.add_theme_font_size_override("font_size", 18)
	layout.add_child(_recipe_title)

	_description_label = Label.new()
	_description_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_description_label.add_theme_font_size_override("font_size", 12)
	_description_label.add_theme_color_override("font_color", Color(0.76, 0.76, 0.70))
	layout.add_child(_description_label)

	_materials_container = VBoxContainer.new()
	_materials_container.add_theme_constant_override("separation", 4)
	layout.add_child(_materials_container)

	_owned_label = Label.new()
	_owned_label.add_theme_font_size_override("font_size", 11)
	layout.add_child(_owned_label)

	_status_label = Label.new()
	_status_label.add_theme_font_size_override("font_size", 11)
	layout.add_child(_status_label)

	_craft_button = Button.new()
	_craft_button.custom_minimum_size = Vector2(0.0, 40.0)
	GameUiStyleFactoryScript.style_button(_craft_button, Color(0.60, 0.49, 0.22))
	_craft_button.pressed.connect(_on_craft_pressed)
	layout.add_child(_craft_button)

func _rebuild_material_rows() -> void:
	if _materials_container == null:
		return

	for child in _materials_container.get_children():
		child.queue_free()

	_material_count_labels.clear()
	var requirements := PlayerCraftingSystem.get_recipe_requirements(_recipe_id)

	for material_id in requirements.keys():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 7)
		_materials_container.add_child(row)

		var swatch := ColorRect.new()
		swatch.custom_minimum_size = Vector2(14.0, 14.0)
		swatch.color = ItemDisplayCatalogScript.get_item_color(material_id)
		swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(swatch)

		var name_label := Label.new()
		name_label.text = ItemDisplayCatalogScript.get_display_name(material_id)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.add_theme_font_size_override("font_size", 12)
		row.add_child(name_label)

		var count_label := Label.new()
		count_label.custom_minimum_size = Vector2(64.0, 0.0)
		count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		count_label.add_theme_font_size_override("font_size", 12)
		row.add_child(count_label)
		_material_count_labels[material_id] = count_label

func _on_craft_pressed() -> void:
	craft_requested.emit(_recipe_id)
