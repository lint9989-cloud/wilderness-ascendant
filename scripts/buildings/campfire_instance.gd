class_name CampfireInstance
extends Node2D

@export_range(64.0, 320.0, 8.0) var protection_radius: float = 176.0

var _flicker_time: float = 0.0

func _process(delta: float) -> void:
	_flicker_time += delta
	queue_redraw()

## Returns true when a world position is inside this fire's protection radius.
func protects_position(world_position: Vector2) -> bool:
	return global_position.distance_to(world_position) <= protection_radius

func _draw() -> void:
	var flicker := sin(_flicker_time * 9.0) * 1.5

	draw_circle(Vector2(0.0, 1.0), 34.0 + flicker, Color(1.0, 0.54, 0.16, 0.08))
	draw_circle(Vector2(0.0, 2.0), 22.0, Color(1.0, 0.34, 0.08, 0.10))

	for index in range(8):
		var angle := TAU * float(index) / 8.0
		var stone_position := Vector2(cos(angle), sin(angle) * 0.48) * 18.0
		draw_circle(stone_position + Vector2(0.0, 8.0), 5.0, Color(0.36, 0.34, 0.31))

	draw_line(Vector2(-13.0, 9.0), Vector2(12.0, -1.0), Color(0.30, 0.14, 0.07), 6.0)
	draw_line(Vector2(-12.0, -1.0), Vector2(13.0, 9.0), Color(0.38, 0.18, 0.08), 6.0)
	draw_colored_polygon(
		[
			Vector2(-10.0, 3.0),
			Vector2(-5.0, -15.0 - flicker),
			Vector2(0.0, -8.0),
			Vector2(5.0, -25.0 + flicker),
			Vector2(11.0, 3.0),
		],
		Color(0.95, 0.28, 0.06)
	)
	draw_colored_polygon(
		[
			Vector2(-5.0, 3.0),
			Vector2(0.0, -12.0 + flicker),
			Vector2(5.0, 3.0),
		],
		Color(1.0, 0.78, 0.18)
	)
