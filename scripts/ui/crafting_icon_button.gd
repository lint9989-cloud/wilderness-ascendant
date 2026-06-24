class_name CraftingIconButton
extends Button

var icon_id: String = ""
var icon_color: Color = Color(0.82, 0.80, 0.70)
var is_unavailable: bool = false
var show_ready_badge: bool = false

func _ready() -> void:
	text = ""
	focus_mode = Control.FOCUS_ALL
	queue_redraw()

## Configures the symbolic icon and accent used by this reusable crafting button.
func configure(next_icon_id: String, next_icon_color: Color) -> void:
	icon_id = next_icon_id
	icon_color = next_icon_color
	queue_redraw()

## Marks the icon as unavailable while keeping it selectable for requirement inspection.
func set_unavailable(unavailable: bool) -> void:
	is_unavailable = unavailable
	queue_redraw()

## Shows a small readiness marker when at least one recipe can be crafted.
func set_ready_badge(is_ready: bool) -> void:
	show_ready_badge = is_ready
	queue_redraw()

func _draw() -> void:
	var draw_color := Color(0.39, 0.40, 0.38) if is_unavailable else icon_color
	var center := Vector2(size.x * 0.5, size.y * 0.5)
	var icon_scale := minf(size.x, size.y) / 52.0

	match icon_id:
		"all":
			_draw_grid_icon(center, draw_color, icon_scale)
		"tools":
			_draw_tools_icon(center, draw_color, icon_scale)
		"light", PlayerCraftingSystem.CAMPFIRE:
			_draw_fire_icon(center, draw_color, icon_scale)
		"camp":
			_draw_camp_icon(center, draw_color, icon_scale)
		PlayerCraftingSystem.STONE_AXE:
			_draw_axe_icon(center, draw_color, icon_scale)
		PlayerCraftingSystem.STONE_PICKAXE:
			_draw_pickaxe_icon(center, draw_color, icon_scale)
		PlayerCraftingSystem.STRAW_MAT:
			_draw_mat_icon(center, draw_color, icon_scale)
		PlayerCraftingSystem.SIMPLE_CHEST:
			_draw_chest_icon(center, draw_color, icon_scale)
		_:
			draw_circle(center, 12.0 * icon_scale, draw_color)

	if show_ready_badge:
		draw_circle(Vector2(size.x - 9.0, 9.0), 5.0, Color(0.48, 0.86, 0.36))
		draw_arc(Vector2(size.x - 9.0, 9.0), 6.5, 0.0, TAU, 16, Color(0.05, 0.08, 0.05), 1.0)

func _draw_grid_icon(center: Vector2, color: Color, icon_scale: float) -> void:
	var cell_size := 9.0 * icon_scale
	var gap := 4.0 * icon_scale
	var start := center - Vector2(cell_size + gap * 0.5, cell_size + gap * 0.5)

	for x in range(2):
		for y in range(2):
			var position := start + Vector2(float(x), float(y)) * (cell_size + gap)
			draw_rect(Rect2(position, Vector2.ONE * cell_size), color, false, 2.0 * icon_scale)

func _draw_tools_icon(center: Vector2, color: Color, icon_scale: float) -> void:
	draw_line(center + Vector2(-13.0, 15.0) * icon_scale, center + Vector2(12.0, -14.0) * icon_scale, color, 4.0 * icon_scale)
	draw_line(center + Vector2(-13.0, -11.0) * icon_scale, center + Vector2(14.0, 14.0) * icon_scale, color, 4.0 * icon_scale)
	draw_line(center + Vector2(-18.0, -13.0) * icon_scale, center + Vector2(-7.0, -4.0) * icon_scale, color, 5.0 * icon_scale)
	draw_circle(center + Vector2(14.0, 14.0) * icon_scale, 4.0 * icon_scale, color)

func _draw_fire_icon(center: Vector2, color: Color, icon_scale: float) -> void:
	draw_colored_polygon(
		[
			center + Vector2(-13.0, 16.0) * icon_scale,
			center + Vector2(-9.0, -3.0) * icon_scale,
			center + Vector2(-2.0, 2.0) * icon_scale,
			center + Vector2(4.0, -18.0) * icon_scale,
			center + Vector2(14.0, 4.0) * icon_scale,
			center + Vector2(10.0, 16.0) * icon_scale,
		],
		color
	)
	draw_line(center + Vector2(-15.0, 18.0) * icon_scale, center + Vector2(15.0, 18.0) * icon_scale, color.darkened(0.28), 4.0 * icon_scale)

func _draw_camp_icon(center: Vector2, color: Color, icon_scale: float) -> void:
	var points := PackedVector2Array([
		center + Vector2(-19.0, 15.0) * icon_scale,
		center + Vector2(0.0, -16.0) * icon_scale,
		center + Vector2(19.0, 15.0) * icon_scale,
	])
	draw_polyline(points, color, 4.0 * icon_scale)
	draw_line(center + Vector2(0.0, -16.0) * icon_scale, center + Vector2(0.0, 15.0) * icon_scale, color, 2.0 * icon_scale)
	draw_line(center + Vector2(-19.0, 15.0) * icon_scale, center + Vector2(19.0, 15.0) * icon_scale, color, 3.0 * icon_scale)

func _draw_axe_icon(center: Vector2, color: Color, icon_scale: float) -> void:
	draw_line(center + Vector2(-10.0, 17.0) * icon_scale, center + Vector2(7.0, -14.0) * icon_scale, color.darkened(0.28), 5.0 * icon_scale)
	draw_colored_polygon(
		[
			center + Vector2(3.0, -18.0) * icon_scale,
			center + Vector2(18.0, -12.0) * icon_scale,
			center + Vector2(12.0, 2.0) * icon_scale,
			center + Vector2(2.0, -4.0) * icon_scale,
		],
		color
	)

func _draw_pickaxe_icon(center: Vector2, color: Color, icon_scale: float) -> void:
	draw_line(center + Vector2(0.0, -10.0) * icon_scale, center + Vector2(0.0, 19.0) * icon_scale, color.darkened(0.28), 5.0 * icon_scale)
	draw_line(center + Vector2(-18.0, -10.0) * icon_scale, center + Vector2(18.0, -10.0) * icon_scale, color, 5.0 * icon_scale)
	draw_line(center + Vector2(-18.0, -10.0) * icon_scale, center + Vector2(-12.0, -3.0) * icon_scale, color, 3.0 * icon_scale)
	draw_line(center + Vector2(18.0, -10.0) * icon_scale, center + Vector2(12.0, -3.0) * icon_scale, color, 3.0 * icon_scale)

func _draw_mat_icon(center: Vector2, color: Color, icon_scale: float) -> void:
	var rect := Rect2(center + Vector2(-20.0, -13.0) * icon_scale, Vector2(40.0, 26.0) * icon_scale)
	draw_rect(rect, color, false, 3.0 * icon_scale)

	for index in range(1, 4):
		var y := rect.position.y + rect.size.y * float(index) / 4.0
		draw_line(Vector2(rect.position.x, y), Vector2(rect.end.x, y), color.darkened(0.18), 1.5 * icon_scale)

func _draw_chest_icon(center: Vector2, color: Color, icon_scale: float) -> void:
	var body := Rect2(center + Vector2(-19.0, -7.0) * icon_scale, Vector2(38.0, 25.0) * icon_scale)
	draw_rect(body, color, false, 3.0 * icon_scale)
	draw_line(center + Vector2(-19.0, -8.0) * icon_scale, center + Vector2(-12.0, -16.0) * icon_scale, color, 3.0 * icon_scale)
	draw_line(center + Vector2(-12.0, -16.0) * icon_scale, center + Vector2(12.0, -16.0) * icon_scale, color, 3.0 * icon_scale)
	draw_line(center + Vector2(12.0, -16.0) * icon_scale, center + Vector2(19.0, -8.0) * icon_scale, color, 3.0 * icon_scale)
	draw_rect(Rect2(center + Vector2(-3.0, 0.0) * icon_scale, Vector2(6.0, 8.0) * icon_scale), color, true)
