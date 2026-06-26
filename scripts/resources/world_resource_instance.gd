class_name WorldResourceInstance
extends Node2D

const MaterialCatalogScript := preload("res://scripts/resources/material_catalog.gd")

@export var resource_type: String = WorldResourceType.TREE
@export var gather_amount: int = 1
@export var required_tool_id: String = ""

var marker_id: String = ""
var cell_position: Vector2i = Vector2i.ZERO
var is_gathered: bool = false

## Applies logical marker data to this visual and interactive resource node.
func setup_from_marker(marker: WorldResourceMarkerData, scene_position: Vector2) -> void:
	marker_id = marker.id
	resource_type = marker.resource_type
	cell_position = marker.cell_position
	if marker.gather_amount > 0:
		gather_amount = marker.gather_amount
	position = scene_position
	is_gathered = false
	visible = true
	add_to_group("gatherable_resource")
	queue_redraw()

## Returns true while this resource can still be gathered.
func can_gather() -> bool:
	return not is_gathered

## Returns true when the resource is available and the inventory meets its tool requirement.
func can_gather_with(inventory: PlayerInventory) -> bool:
	if not can_gather():
		return false

	return required_tool_id.is_empty() or (inventory != null and inventory.has_item(required_tool_id))

## Returns the tool item required to gather this resource, or an empty string for hand gathering.
func get_required_tool_id() -> String:
	return required_tool_id

## Returns a catalog-backed display name for this gatherable resource.
func get_display_name() -> String:
	if MaterialCatalogScript.has_material(resource_type):
		return MaterialCatalogScript.get_display_name(resource_type)

	return resource_type

## Marks this resource as gathered and returns the item id it yields.
func gather() -> String:
	if is_gathered:
		return ""

	is_gathered = true
	visible = false
	remove_from_group("gatherable_resource")
	queue_redraw()
	return resource_type

func _draw() -> void:
	if is_gathered:
		return

	match resource_type:
		WorldResourceType.TREE:
			_draw_tree()
		WorldResourceType.STONE:
			_draw_stone()
		WorldResourceType.GRASS:
			_draw_grass()
		WorldResourceType.FOOD:
			_draw_food()
		_:
			_draw_generic_material()

func _draw_tree() -> void:
	draw_circle(Vector2(0.0, 12.0), 12.0, Color(0.0, 0.0, 0.0, 0.18))
	draw_rect(Rect2(Vector2(-5.0, -4.0), Vector2(10.0, 24.0)), Color(0.35, 0.20, 0.10), true)
	draw_circle(Vector2(-10.0, -16.0), 15.0, Color(0.08, 0.35, 0.12))
	draw_circle(Vector2(10.0, -17.0), 15.0, Color(0.10, 0.42, 0.16))
	draw_circle(Vector2(0.0, -30.0), 17.0, Color(0.12, 0.50, 0.20))

func _draw_stone() -> void:
	draw_circle(Vector2(0.0, 10.0), 11.0, Color(0.0, 0.0, 0.0, 0.16))
	draw_polygon(
		[
			Vector2(-16.0, 8.0),
			Vector2(-9.0, -9.0),
			Vector2(7.0, -14.0),
			Vector2(18.0, 2.0),
			Vector2(10.0, 14.0),
			Vector2(-8.0, 15.0),
		],
		[Color(0.48, 0.50, 0.48)]
	)
	draw_line(Vector2(-8.0, -2.0), Vector2(7.0, -8.0), Color(0.68, 0.70, 0.66), 2.0)

func _draw_grass() -> void:
	draw_circle(Vector2(0.0, 8.0), 8.0, Color(0.0, 0.0, 0.0, 0.12))

	for index in range(6):
		var x_offset := -12.0 + float(index) * 4.8
		var top := Vector2(x_offset * 0.35, -18.0 + float(index % 2) * 4.0)
		draw_line(Vector2(x_offset, 8.0), top, Color(0.45, 0.68, 0.20), 2.0)

func _draw_food() -> void:
	draw_circle(Vector2(0.0, 7.0), 9.0, Color(0.0, 0.0, 0.0, 0.13))
	draw_line(Vector2(0.0, 8.0), Vector2(0.0, -16.0), Color(0.22, 0.45, 0.16), 2.0)
	draw_circle(Vector2(-8.0, -4.0), 5.5, Color(0.86, 0.18, 0.16))
	draw_circle(Vector2(7.0, -8.0), 5.5, Color(0.92, 0.28, 0.18))
	draw_circle(Vector2(3.0, 2.0), 5.0, Color(0.95, 0.38, 0.20))

func _draw_generic_material() -> void:
	var color := _get_generic_material_color()
	var accent := color.lightened(0.22)
	var shadow := Color(0.0, 0.0, 0.0, 0.14)

	draw_circle(Vector2(0.0, 8.0), 10.0, shadow)
	draw_polygon(
		[
			Vector2(-13.0, 6.0),
			Vector2(-6.0, -13.0),
			Vector2(8.0, -15.0),
			Vector2(15.0, 2.0),
			Vector2(5.0, 14.0),
			Vector2(-10.0, 13.0),
		],
		[color]
	)
	draw_line(Vector2(-6.0, -5.0), Vector2(8.0, -10.0), accent, 2.0)
	draw_circle(Vector2(5.0, 0.0), 3.5, accent)

func _get_generic_material_color() -> Color:
	var hash_value := 23

	for index in range(resource_type.length()):
		hash_value = (hash_value * 31 + resource_type.unicode_at(index)) % 360

	return Color.from_hsv(float(hash_value) / 360.0, 0.58, 0.88)
