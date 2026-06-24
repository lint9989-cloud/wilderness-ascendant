class_name DayNightCanvasModulate
extends CanvasModulate

@export var time_system_path: NodePath
@export var day_color: Color = Color(1.0, 1.0, 1.0, 1.0)
@export var dawn_color: Color = Color(0.92, 0.82, 0.72, 1.0)
@export var dusk_color: Color = Color(0.72, 0.62, 0.70, 1.0)
@export var night_color: Color = Color(0.42, 0.48, 0.64, 1.0)

var _time_system: WorldTimeSystem

func _ready() -> void:
	_time_system = get_node_or_null(time_system_path) as WorldTimeSystem

	if _time_system == null:
		push_warning("DayNightCanvasModulate could not find a WorldTimeSystem node.")

func _process(_delta: float) -> void:
	if _time_system == null:
		return

	color = sample_cycle_color(_time_system.time_of_day)

## Returns the world tint for a normalized time without changing the clock.
func sample_cycle_color(normalized_time: float) -> Color:
	var time_value := clampf(normalized_time, 0.0, 1.0)

	if time_value < WorldTimeSystem.DAWN_START:
		return night_color

	if time_value < 0.24:
		return night_color.lerp(dawn_color, inverse_lerp(WorldTimeSystem.DAWN_START, 0.24, time_value))

	if time_value < WorldTimeSystem.DAY_START:
		return dawn_color.lerp(day_color, inverse_lerp(0.24, WorldTimeSystem.DAY_START, time_value))

	if time_value < WorldTimeSystem.DUSK_START:
		return day_color

	if time_value < 0.72:
		return day_color.lerp(dusk_color, inverse_lerp(WorldTimeSystem.DUSK_START, 0.72, time_value))

	if time_value < WorldTimeSystem.NIGHT_START:
		return dusk_color.lerp(night_color, inverse_lerp(0.72, WorldTimeSystem.NIGHT_START, time_value))

	return night_color
