class_name BuildingInstance
extends Node2D

const BuildingCatalogScript := preload("res://scripts/buildings/building_catalog.gd")

var building_id: String = ""
var display_name: String = ""
var protection_radius: float = 0.0

## Copies catalog data into this visual building instance.
func setup_from_definition(definition: RefCounted) -> void:
	if definition == null:
		building_id = ""
		display_name = ""
		protection_radius = 0.0
		queue_redraw()
		return

	building_id = String(definition.get("id"))
	display_name = String(definition.get("display_name"))
	protection_radius = maxf(float(definition.get("protection_radius")), 0.0)
	queue_redraw()

## Returns true when a world position is inside this building's protection radius.
func protects_position(world_position: Vector2) -> bool:
	return protection_radius > 0.0 and global_position.distance_to(world_position) <= protection_radius

func _draw() -> void:
	var base_color: Color = _get_color()
	var outline_color: Color = Color(0.10, 0.09, 0.08, 0.95)
	var shadow_color: Color = Color(0.0, 0.0, 0.0, 0.18)
	var body_rect: Rect2 = Rect2(Vector2(-22.0, -24.0), Vector2(44.0, 44.0))

	draw_circle(Vector2(0.0, 14.0), 28.0, shadow_color)
	draw_colored_polygon(
		[
			Vector2(-26.0, -10.0),
			Vector2(0.0, -34.0),
			Vector2(26.0, -10.0),
		],
		base_color.darkened(0.18)
	)
	draw_rect(body_rect, base_color, true)
	draw_rect(body_rect, outline_color, false, 2.0)
	draw_line(Vector2(-26.0, -10.0), Vector2(0.0, -34.0), outline_color, 2.0)
	draw_line(Vector2(0.0, -34.0), Vector2(26.0, -10.0), outline_color, 2.0)
	draw_rect(Rect2(Vector2(-6.0, -2.0), Vector2(12.0, 22.0)), base_color.darkened(0.35), true)

	if protection_radius > 0.0:
		draw_arc(Vector2.ZERO, 36.0, -PI * 0.92, -PI * 0.08, 24, Color(0.62, 0.86, 1.0, 0.72), 3.0)

func _get_color() -> Color:
	match building_id:
		BuildingCatalogScript.CAMPFIRE:
			return Color(0.95, 0.36, 0.12)
		BuildingCatalogScript.ALCHEMY_FURNACE:
			return Color(0.48, 0.34, 0.68)
		BuildingCatalogScript.FORGE:
			return Color(0.50, 0.45, 0.38)
		BuildingCatalogScript.GHOST_LAMP:
			return Color(0.38, 0.72, 0.92)
		BuildingCatalogScript.HERB_GARDEN:
			return Color(0.30, 0.58, 0.28)
		_:
			return Color(0.58, 0.48, 0.34)
