class_name WorldTimeSystem
extends Node

signal period_changed(period_id: int)
signal day_changed(day_number: int)

enum Period {
	DAWN,
	DAY,
	DUSK,
	NIGHT,
}

const DAWN_START: float = 0.20
const DAY_START: float = 0.28
const DUSK_START: float = 0.68
const NIGHT_START: float = 0.76

@export_range(60.0, 3600.0, 1.0) var day_length_seconds: float = 600.0
@export_range(0.0, 1.0, 0.01) var start_time_of_day: float = 0.30
@export_range(0.0, 20.0, 0.1) var time_scale: float = 1.0
@export var auto_advance: bool = true

var day_number: int = 1
var time_of_day: float = 0.30
var _current_period: int = Period.DAY

func _ready() -> void:
	reset_clock()

func _process(delta: float) -> void:
	if auto_advance:
		advance_time(delta)

## Resets the clock to day one and the configured starting time.
func reset_clock() -> void:
	day_number = 1
	time_of_day = clampf(start_time_of_day, 0.0, 0.999999)
	_current_period = get_period()

## Advances world time by real seconds using the configured day length and scale.
func advance_time(delta: float) -> void:
	if delta <= 0.0 or time_scale <= 0.0 or day_length_seconds <= 0.0:
		return

	var previous_period := _current_period
	var normalized_delta := delta * time_scale / day_length_seconds
	var unwrapped_time := time_of_day + normalized_delta
	var elapsed_days := floori(unwrapped_time)

	if elapsed_days > 0:
		day_number += elapsed_days
		day_changed.emit(day_number)

	time_of_day = fposmod(unwrapped_time, 1.0)
	_current_period = get_period()

	if _current_period != previous_period:
		period_changed.emit(_current_period)

## Sets the normalized time of day for tests, saves, and debug controls.
func set_time_of_day(normalized_time: float) -> void:
	var previous_period := _current_period
	time_of_day = clampf(normalized_time, 0.0, 0.999999)
	_current_period = get_period()

	if _current_period != previous_period:
		period_changed.emit(_current_period)

## Returns the current dawn, day, dusk, or night period id.
func get_period() -> int:
	if time_of_day >= DAWN_START and time_of_day < DAY_START:
		return Period.DAWN

	if time_of_day >= DAY_START and time_of_day < DUSK_START:
		return Period.DAY

	if time_of_day >= DUSK_START and time_of_day < NIGHT_START:
		return Period.DUSK

	return Period.NIGHT

## Returns true only during the night pressure period.
func is_night() -> bool:
	return get_period() == Period.NIGHT

## Returns the player-facing name of the current time period.
func get_period_display_name() -> String:
	match get_period():
		Period.DAWN:
			return "清晨"
		Period.DAY:
			return "白昼"
		Period.DUSK:
			return "黄昏"
		Period.NIGHT:
			return "夜晚"
		_:
			return "未知"

## Returns the current world clock as a 24-hour HH:MM string.
func get_clock_text() -> String:
	var total_minutes := floori(time_of_day * 24.0 * 60.0)
	var hour := total_minutes / 60
	var minute := total_minutes % 60
	return "%02d:%02d" % [hour, minute]
